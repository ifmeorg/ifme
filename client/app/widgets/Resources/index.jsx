// @flow
import React, {
  useState, useEffect, useRef, useMemo,
} from 'react';
import type { Node } from 'react';
import { I18n } from 'libs/i18n';
import { Resource } from 'components/Resource';
import { Tag } from 'components/Tag';
import type { Checkbox } from 'components/Input/utils';
import { InputTag } from 'components/Input/InputTag';
import { LoadMoreButton } from 'components/LoadMoreButton';
import HistoryLib from 'libs/history';
import css from './Resources.scss';

const RESOURCES_PER_PAGE = 12;

type ResourceProp = {
  name: string,
  link: string,
  tags: string[],
  languages: string[],
  locations?: string[],
};

export type Props = {
  resources: ResourceProp[],
  keywords: string[],
  history?: {
    replace: (args: { pathname: string, search: string }) => void,
  },
};

export type State = {
  checkboxes: Checkbox[],
  resourcesDisplayed: number,
  lastPage: boolean,
  filteredResources: ResourceProp[],
};

const sortAlpha = (checkboxes: Checkbox[]): Checkbox[] =>
  // eslint-disable-next-line implicit-arrow-linebreak
  checkboxes.sort((a: Checkbox, b: Checkbox) => {
    const aLabel = a.label.toLowerCase();
    const bLabel = b.label.toLowerCase();
    if (aLabel < bLabel) return -1;
    return aLabel > bLabel ? 1 : 0;
  });

const getPopularTags = (onSelect: (label: string) => void) => {
  const tags = [
    'addiction',
    'android',
    'asian',
    'bereavement',
    'black_people',
    'black_women',
    'communities',
    'domestic_violence',
    'east_asian',
    'education',
    'goal_tracking',
    'grief',
    'ios',
    'latinx',
    'lgbt',
    'indigenous',
    'mood_tracking',
    'pacific_islander',
    'people_of_colour',
    'self_care',
    'sexual_assault_survivors',
    'south_asian',
    'southeast_asian',
    'therapy',
    'veterans',
    'women',
    'women_of_colour',
  ];

  // resources carry translated tags, so select by what the tag says
  return tags.map((tag) => {
    const label = I18n.t(`pages.resources.tags.${tag}`);
    return <Tag normal label={label} key={tag} onClick={() => onSelect(label)} />;
  });
};

const infoDescription = (onSelect: (label: string) => void) => (
  <center className={css.marginBottom}>
    {I18n.t('pages.resources.description')}
    <p>
      <a
        href={`/resources?filter[]=${I18n.t('pages.resources.tags.hotlines')}`}
      >
        {I18n.t('pages.resources.emergency')}
      </a>
    </p>
    <div className={`${css.tinyTitle} ${css.smallMarginBottom}`}>
      {I18n.t('pages.resources.popular_tags')}
    </div>
    <p>{getPopularTags(onSelect)}</p>
  </center>
);

const getResourceTags = (resource: ResourceProp): string[] => [
  ...resource.tags,
  ...resource.languages,
  ...(resource.locations || []),
];

const createCheckboxes = (resources: ResourceProp[], keywords: string[]) => {
  const tagsList = [...new Set(resources.flatMap(getResourceTags))];
  return sortAlpha(
    tagsList.map((tag: string) => ({
      id: tag,
      value: tag,
      label: tag,
      checked: keywords.some(
        (keyword) => keyword.toLowerCase() === tag.toLowerCase(),
      ),
    })),
  );
};

const filterList = (
  checkboxes: Checkbox[],
  resources: ResourceProp[],
): ResourceProp[] => {
  const selectedCheckboxes: Checkbox[] = checkboxes.filter(
    (checkbox: Checkbox) => !!checkbox.checked,
  );
  return resources.filter((resource: ResourceProp) => {
    const tags = getResourceTags(resource);
    const tagCheck = selectedCheckboxes.map((checkbox: Checkbox) =>
      // eslint-disable-next-line implicit-arrow-linebreak
      tags.includes(checkbox.id));
    return selectedCheckboxes.length > 0 ? tagCheck.includes(true) : true;
  });
};

export const Resources = ({
  resources,
  keywords,
  history = HistoryLib,
}: Props): Node => {
  const [checkboxes, setCheckboxes] = useState<Checkbox[]>(() =>
    // eslint-disable-next-line implicit-arrow-linebreak
    createCheckboxes(resources, keywords));
  const filteredResources = useMemo(
    () => filterList(checkboxes, resources),
    [checkboxes, resources],
  );
  const [resourcesDisplayed, setResourcesDisplayed] = useState<number>(
    Math.min(RESOURCES_PER_PAGE, filteredResources.length),
  );
  const [lastPage, setLastPage] = useState<boolean>(
    filteredResources.length <= RESOURCES_PER_PAGE,
  );

  const searchRef = useRef<?HTMLDivElement>(null);

  useEffect(() => {
    if (checkboxes.some((checkbox) => checkbox.checked)) {
      searchRef.current?.scrollIntoView();
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  useEffect(() => {
    const checkedCheckboxes = checkboxes.filter((checkbox) => checkbox.checked);

    if (checkedCheckboxes.length > 0) {
      const tags = checkedCheckboxes.map((checkbox) => checkbox.value);

      history.replace({
        pathname: '/resources',
        search: `?filter[]=${tags.join('&filter[]=')}`,
      });
    } else {
      history.replace({ pathname: '/resources', search: '' });
    }
  }, [history, checkboxes]);

  useEffect(() => {
    setLastPage(filteredResources.length <= RESOURCES_PER_PAGE);
    setResourcesDisplayed(
      Math.min(RESOURCES_PER_PAGE, filteredResources.length),
    );
  }, [filteredResources]);

  const checkboxChange = (box: Checkbox) => {
    setCheckboxes(
      checkboxes.map((checkbox) => (checkbox.id === box.id ? box : checkbox)),
    );
  };

  const updateTagFilter = (tagLabel: string) => {
    const updatedBoxes: Checkbox[] = checkboxes.map((box: Checkbox) =>
      // eslint-disable-next-line implicit-arrow-linebreak
      (box.label === tagLabel ? ({ ...box, checked: true }: Checkbox) : box));
    setCheckboxes(updatedBoxes);
  };

  // a popular tag replaces the current filters
  const showOnly = (tagLabel: string) => {
    setCheckboxes(
      checkboxes.map((box: Checkbox) => ({
        ...box,
        checked: box.label.toLowerCase() === tagLabel.toLowerCase(),
      })),
    );
    searchRef.current?.scrollIntoView();
  };

  const onClick = () => {
    const updatedResourcesDisplayed = Math.min(
      filteredResources.length - resourcesDisplayed,
      RESOURCES_PER_PAGE,
    ) + resourcesDisplayed;

    setResourcesDisplayed(updatedResourcesDisplayed);
    setLastPage(filteredResources.length === updatedResourcesDisplayed);
  };

  const displayTags = () => (
    <>
      <center className={css.marginTop} aria-live="polite">
        {`${Math.min(resourcesDisplayed, resources.length)} ${I18n.t('of')} ${
          filteredResources.length
        } ${I18n.t('navigation.resources').toLowerCase()}`}
      </center>
      <section className={`${css.gridThree} ${css.marginTop}`}>
        {filteredResources
          .slice(0, resourcesDisplayed)
          .map((resource: ResourceProp) => (
            <article
              className={`Resource ${css.gridThreeItem}`}
              key={resource.link}
            >
              <Resource
                tagged
                tags={getResourceTags(resource)}
                title={resource.name}
                link={resource.link}
                updateTagFilter={(tagLabel) => {
                  updateTagFilter(tagLabel);
                }}
              />
            </article>
          ))}
      </section>
      {!lastPage && <LoadMoreButton onClick={onClick} />}
    </>
  );

  return (
    <>
      {infoDescription(showOnly)}
      <div ref={searchRef} className={css.search}>
        <InputTag
          id="resourceTags"
          name="resourceTags"
          ariaLabel={I18n.t('search.search_by_tags')}
          placeholder={I18n.t('search.search_by_tags')}
          checkboxes={checkboxes}
          onCheckboxChange={(box) => checkboxChange(box)}
        />
      </div>
      {displayTags()}
    </>
  );
};

export default ({ resources, keywords, history }: Props): Node => (
  <Resources resources={resources} keywords={keywords} history={history} />
);
